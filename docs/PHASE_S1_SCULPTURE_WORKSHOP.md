# RiftHarvest Phase S1 — Procedural Sculpture Engine

The independent Sculpture Workshop contains three original stone figures. Start it in a local Roblox Studio Play session for client-side EditableMesh rendering. S1 is ready for inspection. The existing cemetery, Broken Seraph, architecture, terrain, mechanisms and gameplay keep their existing source and mappings.

## Sculptures

| Exhibit | Sculptural design | Workshop X |
| --- | --- | ---: |
| Knight of Vaeltharyn | Upright guard with an offset stance, visored bascinet, ridged breastplate, heraldic relief, overlapping shoulder and waist plates, hinged tassets over the thighs, articulated sabatons and a point-down ceremonial sword | −27 |
| Guardian of the Last Light | Bowed head inside a thick, recessed hood. The mantle drops over the shoulders, wool gathers around the bent elbows, and the hem follows the forward knee. A clasp and piping define the mantle. The planted staff carries a carved open circlet. | 0 |
| Celestial Seraph | A weighted stance, one hand at the chest and the other offered low. A single chiton falls over fitted sandals. The wings sweep around a tapered leading edge with 11 primaries, 9 secondaries and 36 coverts per wing, including 5 dorsal coverts. | 27 |

All three face toward positive Roblox Z. Their exhibit anchors are at Y=0.1 and Z=−5. Each granite plinth has a chamfered footing, narrower shaft and projecting crown. The feet and the sword or staff make contact with the crown. The workshop uses three invisible, anchored server colliders at each exhibit for the footing, pedestal and body. Narrow weapons, fingers and wings are visual surfaces with clear walking space around them.

## Source and exports

| Path | Contents |
| --- | --- |
| `scripts/sculpture_geometry.py` | Closed triangulated section lofts, swept profiles, transported cross-sections and area-weighted vertex normals |
| `scripts/sculpture_models.py` | Pose, anatomy, face relief, fabric folds, plate armor, implements, wing feather profiles and material palette |
| `scripts/build_sculpture_assets.py` | Deterministic export and validation of OBJ, MTL, manifest, compact Luau mesh buffers and shared exhibit data |
| `scripts/sculpture_blender.py` | Blender scene generation from the same vertices and faces, including custom normals, procedural stone grain, lights and camera |
| `assets/sculpture-s1/` | Three triangulated OBJ files, shared MTL and manifest with per-surface counts, bounds and SHA-256 digests |
| `preview/sculpture-workshop/` | Studio server exhibit, client renderer, generated mesh buffers and shared catalog |
| `sculpture-workshop.project.json` | Independent Rojo preview |
| `outputs/RiftHarvest-SculptureS1.rbxlx` | Local Workshop place |

### Geometry and parameters

| Statue including plinth | Vertices | Triangles | Closed shells | MeshParts | Overall height |
| --- | ---: | ---: | ---: | ---: | ---: |
| Knight | 12,070 | 23,892 | 62 | 3 | 11.37 studs |
| Guardian | 10,194 | 20,260 | 32 | 3 | 11.59 studs |
| Seraph | 19,346 | 38,068 | 156 | 5 | 13.01 studs |
| **Total** | **41,610** | **82,220** | **250** | **11** | |

- Seed **19051** with fixed offsets for robe folds, wing variation and left/right asymmetry. Head sections follow jaw, cheek, forehead and cranium landmarks. Offset relief sculpts the orbital sockets, eyelids, nasal ridge, nostrils and lips into one surface. Finger meshes follow individual knuckles with an opposed thumb.
- Authoring coordinates use meters, Z up and −Y forward. Runtime maps `(x, y, z)` to `(x, z, -y)` at **5 studs per meter**. The plinth top is **0.448 m** above the exhibit origin. The seraph spans approximately **19.29 studs**.
- Facial sampling uses 56 points around each horizontal section, with a 34-step height grid and explicit landmark sections. Robe folds use seeded ridge phases and changing depth along the silhouette. Each feather has an asymmetric tapered vane with camber and a raised shaft. Front coverts overlap in staggered rows. Rear coverts dress the visible shoulder join.
- Indexed meshes share vertices within each closed shell. The exporter packs position at **1/1024 stud**, normals as signed 16-bit unit vectors, and indices as unsigned 16-bit integers. The largest single runtime mesh holds **15,208 triangles**. The workshop caps groups at 16,000 triangles within Roblox's per-EditableMesh limit of 20,000. [Roblox EditableMesh reference](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)
- The client builds each group in a temporary editable mesh, copies it into fixed-size mesh storage, then releases the temporary allocation. The completed statue appears once its groups finish. Collision stays on the server proxies. If the client exhausts its mesh budget, the workshop frees all gallery meshes and loads the failed exhibit on its own. Use the Inspect prompt at another exhibit to switch. The generated geometry and material assignments are the same in both modes. [Roblox AssetService reference](https://create.roblox.com/docs/reference/engine/classes/AssetService)
- The figures use a smooth Roblox surface with basalt, limestone and marble hues so the modeled relief reads at close range. The plinths retain a textured stone surface. The optional Blender scene includes separate procedural color and bump noise. OBJ includes material assignments and explicit smooth normals.

### Dependencies

| Component | Version or use | License |
| --- | --- | --- |
| Python | 3.14.7 used for the verified export. The geometry and export use the standard library. | Python runtime under the PSF license |
| Blender | 4.2+ authoring path. Use an installed Blender executable for `--blend`. | Blender under GPL |
| geometry3luau | Evaluated in the prior investigation. No revision pinned or code imported in S1. | Boost Software License 1.0 |
| sdf-procedural-toolkit | Evaluated in the prior investigation. No revision pinned or code imported in S1. | MIT |
| robloxMeshTools | Technical reference only. No revision pinned or code imported in S1. | No explicit repository license established |
| MPFB2 | External authoring option from the prior investigation. No version pinned and no dependency in the reproducible S1 pipeline. | GPL-3.0-or-later program, CC0 bundled graphical assets |

Validation used RTK 1.3.0, Graphify 0.9.127, StyLua 2.6.0, Selene 0.33.0, Rojo 7.7.1 and the repository's local Luau CLI tools.

## PowerShell

```powershell
Set-Location E:\RiftHarvest
python scripts/build_sculpture_assets.py
.\.tools\rojo.exe build .\sculpture-workshop.project.json -o .\outputs\RiftHarvest-SculptureS1.rbxlx
python scripts/build_sculpture_assets.py --check --place .\outputs\RiftHarvest-SculptureS1.rbxlx
Start-Process .\outputs\RiftHarvest-SculptureS1.rbxlx
```

If Blender 4.2 or later is installed, build the local review scene with the following command. Use the full executable path if `blender` is absent from PATH. Add `--render` after `--blend` to render the saved scene.

```powershell
blender --background --factory-startup --python .\scripts\build_sculpture_assets.py -- --blend
```

The generated OBJ files can also be opened in Blender with −Y forward and Z up. No native `.blend` was produced during validation because a Blender executable was unavailable on this machine.

## Validation results

| Check | Observed result |
| --- | --- |
| Mesh export and regeneration | Passed. All seven generated files matched on regeneration with LF normalization. Checked nondegenerate triangles before and after packing, edge incidence, winding and positive shell volume, normalized normals, group and statue budgets, physical contact points, and OBJ triangle counts and indices. |
| Luau mesh harness | Passed against all 11 actual payloads. Verified 41,610 vertices and 82,220 faces, centered bounds, smooth normal assignments and cleanup after two injected creation failures. Roblox APIs were substituted in the harness. |
| StyLua, Selene and Luau | All five S1 Luau files reached stable StyLua formatting, passed Selene with zero errors, warnings or parse errors, and compiled. |
| Client budget recovery | The first Studio playtest reported 9 collision passes, then ran out of EditableMesh memory after the Knight and Guardian loaded. The revised Luau harness loaded all 11 fixed-size groups with a peak of one mutable mesh. It also forced a late quota failure, verified that the Seraph loaded in single-exhibit mode, switched between exhibits and checked cleanup under deferred destruction. |
| Rojo | Built the standalone place and verified all five embedded script sources against their exact on-disk mappings. |
| Repository regression | `python scripts/check.py` returned 0 under RTK. Core suites and all city and regional preview source mappings passed, including local E2. The existing two `TimberKit` Luau LSP diagnostics remained. |
| Graphify | Repository `src` scan completed with 712 nodes, 1,483 edges and 54 communities. The separate S1 scan reported 86 nodes, 212 edges and 11 communities. The generated catalog had no modeled symbols. |
| Studio | Native CLI smoke test exited with code −1073741819 before producing a result. Rendering, engine collision and two-client behavior await Studio inspection. |

Each piece is a closed shell. Deliberate joins at fingertips, plates, clothing layers and feather roots use intersecting shells. Cross-shell Boolean repair, automatic retopology, rigging, collision for individual visual details and measured device performance are outside this prototype. Anatomical landmarks and proportions are authored for static sculpture review.

## Studio acceptance checklist

1. Open `outputs/RiftHarvest-SculptureS1.rbxlx` and press **F5**. In **View → Output**, verify `[S1 COLLISION] 9 passed, 0 failed` and `[S1 RESULT] 3/3 sculptures ready | 11 mesh groups`. Check that all three labels read **Mesh ready**. If Output reports that the client reached its mesh budget, use **Inspect** at each label. Verify that each statue appears on demand and the previous one is released.
2. Walk a full circle around each plinth and examine it at eye level and from below. Check contact under both feet and the sword or staff, solid bases, exterior-facing surfaces, smooth curved shading and legibility at normal viewing distance.
3. Inspect the knight's visor, overlapping pauldron and waist lames, gauntlet grip, blade and guard. Check that the pose reads as a person in armor and the sword rests cleanly on the plinth.
4. Inspect the guardian's eyelids, nose, lips, hood opening, sleeve folds, weighted hem and staff grip. Check the silhouette from both sides for hard seams or unsupported surfaces.
5. Inspect the seraph's face, hands, sash and sandals first, then compare each wing from the front and back. Check the swept silhouette, dorsal scapular coverts and feather separation. Verify that cloth seams and wings read clearly in motion around the exhibit.
6. Walk against each plinth and alongside each statue. Confirm the body collision blocks the core, the apron stays walkable, and the wings and implements offer clearance. Jump from each side and check for unexpected invisible ledges or snag points.
7. Run **Server & Clients** with two clients. Confirm all three sculptures render independently on each client, both clients encounter the same collision, and restarting the session rebuilds all groups. Record render time and frame rate at normal graphics settings and any visible drop when viewing the wings close up.

S1 awaits the user's Studio acceptance. The workshop remains separate from accepted places.
