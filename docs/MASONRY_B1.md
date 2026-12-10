# Phase B1.1 — Masonry workshop

Standalone local Studio preview; does not replace or alter the accepted cemetery or kingdom layout. Original unit OBJ meshes are in `assets/kingdom/masonry-b1/`. Import into Blender for refinement. Y is up. Mesh dimensions are scaled at runtime. The matching Luau data is used by a Studio-only EditableMesh renderer. If mesh creation is unavailable, native fallback geometry remains visible. Collision is provided by structural native parts, not the cosmetic mesh. The column collider is conservative; inspect base and cap overlap. Cornices and weathering caps are decorative and not intended to walk on. No external asset IDs.

## Reusable API

`MasonryKit.wall(parent, frame, width, height, thickness, seed)` — local X runs along wall, Y up; frame at ground. Continuous mortar core and staggered stone courses on both faces.

`MasonryKit.column(parent, frame, height, diameter)` — tapered octagonal shaft, plinth and capital.

`MasonryKit.buttress(parent, frame, width, height, depth)` — local +Z projects from wall; stepped stages and weathering caps.

`MasonryKit.cornice(parent, frame, width, height, depth)` — frame at center of molding; decorative profiled courses.

## Acceptance

Open `build/RiftHarvest-MasonryB11.rbxlx`, press F5. Inspect running bond, mortar seams, clipped ends, both faces, sloped buttress caps, octagonal columns, molding and walk-around collision. Output should report floor probe failures 0/12, templates 10/10 and rendered coverage equal to total, not fallback. Client mesh creation and visual quality require Studio testing; no gameplay or production publishing is involved. Use the workshop before integrating these modules into the kingdom in Phase C.

## B1.1 refinements

Four ashlar profiles, staggered variable-width stone courses, clustered shafts, deep base and capital profiles, neck rings, tapered three-sided buttresses and a supported lintel. Stations separated in a larger courtyard. Native fallback geometry remains available; inspect mesh coverage in client Output. No kingdom or cemetery changes.
