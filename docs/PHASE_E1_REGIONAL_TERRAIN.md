# Update 19.0 · E1 Regional Master Planning and Natural Terrain

The user confirmed completion of phases A-D. E1 extends the accepted D10 Vaeltharyn preview from the south crofts. The regional preview uses the same city and fortress source mappings, lighting and streaming settings, with an inspection arrival at the Southwild junction.

The first Studio run stopped after six upper manor chimney-crown stones failed the inherited D3 parcel check. Their northern edge is Z=203.91, so the Noble estate boundary and manor envelope now start at Z=203.75. The site remains inside the Upper Ward and clear of streets and other parcels. The manor and its chimneys retain their original geometry, and E1 still requires every inherited check to pass.

## Existing coordinates and protected areas

X is east, +Z is south, and Y is elevation. All distances are in Roblox studs.

| Accepted area | Survey and protection |
| --- | --- |
| C9 keep and meadow | Fixed at the origin. The segmented meadow occupies X −132 to 132 and Z −160 to 129 at Y=0. Existing city access meets the south meadow at Z=129. |
| C7 foundations and chambers | Basement floors at Y=−14. The treasury, prison, supply cellar and escape passage keep their current retaining walls. Shaft mouths at (−82, 8), (82, 8), (80, −40) and (0, −151) in X/Z remain open. |
| Northern escape | The screen at Z=−156 and the route around it toward the protected western verge remain in the D10 preview. |
| D10 city and South Gate | City terrace X −242 to 242, Z 129 to 588. Elevations transition from Y=0 to Y=6, then to Y=−4 and Y=−10. The South Gate and culvert remain on their established grade. |
| Crofts and road join | The D8 apron occupies X −124 to 124, Z 588 to 740 at Y=−10. The 20-stud road surface ends at Z=740 and Y=−9.98. E1 meets the shared edge at the same elevation. |

E1's terrain allocation is **832 by 784 studs**, X −416 to 416, Z 740 to 1524. The voxel write envelope is Y −64 to 152. Writes begin at the exact grid-aligned croft edge, with no expansion north of it. The legacy Ashen Hollow/Grimhorn gameplay place uses some of the same coordinates. E1 inherits the independent D10 city preview, which keeps those regions in their existing place for later F-phase travel integration.

## Regional layout

| Area | X/Z location | Purpose and access |
| --- | --- | --- |
| South road and staging junction | From (0, 740) to (−104, 1108) | A 20-stud packed route continues from the crofts and rises from Y=−9.98 to Y=4. |
| River, lake and wetlands | River crosses the road near (−88, 961) and drains into the lake at (210, 1092) | A curved channel follows the low valley. Irregular shorelines, a broad southern fringe and a downstream outlet give each water feature a purpose. A 22-stud bridge carries traffic above the river, with approach banks and supported decking. |
| Western woodland | X −256 to −106, Z 1060 to 1290 | A returning trail loops through the forest at Y=4 to 20. Space beside the trail is reserved for future Riverwood trunks and woodland wildlife. |
| Mountains, cliffs and mine | Western ridge around (−324, 1282), mine mouth at (−296, 1210) | The north-facing spur rises behind the woodland. The mine branch approaches from the east at Y=24. A short air-filled passage bends inside the ridge to a marked iron-seam reservation. |
| Eastern lake trail and wildlife margin | From the junction to (181, 1192) | This dry access trail skirts the southern wetlands and leaves quieter shore habitat off the main road. |
| Outpost, shrine and overlook | Outpost near (−10, 1295), shrine near (−176, 1250), overlook near (−250, 1330) | The outpost reserve sits on the rising road to the frontier. The shrine reserve is beside the woodland loop. The overlook reserve has a view over the river and lake and remains a later trail destination. |
| Infested frontier | X 16 to 280, Z 1305 to 1470 | The southern branch leads to a marked approach around (50, 1336). Deeper terrain is held for a future expedition. |

Difficulty bands are planning data. The road and staging junction are the safe tier. The woodland and lake trails are the next tier. The mine, ridge and outpost approach form the next step up before the reserved infested frontier. E1 contains habitat and gathering reservations; E2 and later phases will add the relevant resource, wildlife, and encounter content.

## Generation and performance

Landforms combine a seeded heightfield, rotated ridges, hillside shoulders and river/lake erosion masks. Smooth grading keeps the road and trails on their planned elevations. A volumetric cut forms the mine under a solid ridge cap. Terrain tapers toward the outer allocation edges, away from the planned paths.

The renderer fills independent 64-stud horizontal chunks at the native terrain resolution. It writes only in the reserved E1 bounds and yields between groups of chunks. Vegetation uses deterministic bounded placement and avoids the road, trail shoulders, wet ground, and the cave mouth. D10's existing streaming settings carry forward.

## Studio walkthrough

1. Stop any open playtest and reopen `outputs/RiftHarvest-RegionalE1.rbxlx` from disk. Press **F5**. Output should show zero failures for `[D3 RESULT]`, `[D10 RESULT]` and `[E1 RESULT]`, followed by `[E1 ARRIVAL]`. The arrival is the Southwild junction at X=-104, Z=1108.
2. Follow the main road north across the bridge toward Vaeltharyn. Cross Z=740 at the crofts both ways and verify that the road meets flush and that both road edges remain usable without jumping.
3. Walk the bridge in both directions. View the channel from each bank and follow the dry eastern trail to the wetland overlook. Check the current shoreline, outbound channel and lake visibility.
4. From the junction, follow the west trail through the woodland. Take the mine branch at X=-205, Z=1173 and approach the cliffs and mine mouth at X=-296, Z=1210. Follow the forest loop both ways. Enter the mine along the cut and reach the iron-seam reservation, then walk back out. Verify roof clearance, the turning chamber, and the exit without jumping.
5. Follow the outpost branch to the infested frontier marker. Check that the three branches can be found easily from the junction and that props leave the paths clear.
6. With two Studio clients, pass each other at the bridge and mine approach, then leave and return to the city to check streaming. Revisit the South Gate, culvert and C9, including the basement routes and northern escape. Compare daytime and dusk.

## Changed files

| File | Purpose |
| --- | --- |
| `src/server/RegionalE1Plan.luau` | Region bounds, route elevations, water alignment, mine path, difficulty bands and future reservations. |
| `src/server/RegionalTerrainProfile.luau` | Deterministic hills, erosion, routes, cave clearance, voxel samples and vegetation placement. |
| `src/server/RegionalTerrainWriter.luau` | Grid-aligned native terrain writer with independent liquid occupancy. |
| `src/server/RegionalE1Works.luau` | Accepted-geometry guard, croft seam, bridge, woodland, wetland plants and trail markers. |
| `preview/regional-e1/Boot.server.luau` and `regional-e1.project.json` | E1-only startup and the unchanged inherited D10 dependencies. |
| `src/server/CityPlan.luau`, `src/server/CityResidencePlan.luau` and `tests/city-residences.spec.luau` | Correct and verify the Noble estate envelope around the original chimney crowns. |
| `tests/regional-e1.spec.luau` and `tests/RegionalE1Acceptance.luau` | Offline profile checks and Roblox runtime checks for terrain, routes, water, vegetation and the protected areas. |
| `scripts/check.py` | Adds E1 to Rojo build and exact source-mapping validation. |
| `RIFTHARVEST_CODEX_HANDOFF.md`, `docs/PHASE_E_F_WORLD_ROADMAP.md` and this guide | Records D10 completion and the E1 implementation and inspection checkpoint. |

## Validation results

| Check | Result |
| --- | --- |
| StyLua, Selene and Luau | StyLua stabilized on pass 2. E1 Selene reported zero errors and warnings. Luau compilation passed. |
| Terrain profile specification | Passed 1,269 road and trail samples, 99 mine samples and three water checkpoints. The same seed produced 121 valid tree sites. Sampled surface elevations range from Y=−33.0 to Y=132.5. |
| D3 parcel reproduction | The geometry harness reproduced the six crown pieces outside the original lot at Z=204. With the corrected lot it reported 34 passes and zero failures across 582 modeled floor and clearance samples. |
| Isolated builder harness | Passed 20 checks and 993 modeled route samples. Verified 169 unique chunks containing 2,201,472 voxel records. This harness substitutes modeled ground queries for Roblox rendering and character physics. |
| Preview startup harness | Verified that waiting players spawn at the Southwild junction after E1 succeeds. An injected earlier validation failure still stops generation and restores normal city spawning. |
| Repository and Rojo | Regression suites and all 45 E1 Rojo source mappings passed. The ten accepted city places and the D10 project configuration retained their original SHA-256 checksums. |
| Graphify | Rebuilt with 692 nodes, 1,431 edges and 54 communities. It reported partial extraction of `RegionalE1Works.luau` and `RegionalTerrainProfile.luau`. Both compiled successfully. |
| Studio CLI | Exited with code `-1073741819` before producing a playtest result. Visual, avatar collision, traversal, water rendering and two-client streaming remain part of the manual checklist. |

E2 follows the user's E1 Studio inspection. Native voxel grid and channel API reference. [Roblox Terrain documentation](https://create.roblox.com/docs/reference/engine/classes/Terrain#WriteVoxelChannels)
