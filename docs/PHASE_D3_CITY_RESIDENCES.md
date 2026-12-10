# Update 19.0 · D3 Vaeltharyn residences and manor

D2 was approved to proceed based on its Studio results. D3 adds four intact buildings across the three approved residential parcels. The housing parcel boundaries, street grades and routes, C9 fortress, D2 cistern and drainage remain in place. D3 has a separate local Rojo preview.

## Occupants, purpose and room plan

X is east and +Z is south. The three residential parcels have a common ground elevation of Y=6 studs.

| Building | Center X/Z | Occupants and purpose | Circulation, support and openings |
|---|---:|---|---|
| West family hall house | -79 / 290.7 | Extended household. Shared meals at the hearth, pantry and work bay below, sleeping bays above. The west ward is quiet and close to the district street. | The west street path turns into a shared south-facing yard. Reuses the accepted three-bay Wealden architecture including the six-stud stair, gallery, projecting timber bays, lime infill and clay roof carried by the house frame. The rear hearth and window openings serve the associated rooms. |
| Weaver's house | 69 / 286 | A household weaving wool for sale. Loom and daylight from the front work window; yarn storage at the rear. Hearth at the back, sleeping and storage above. | Customers enter from the east ward yard and reach the workroom. Residents turn onto a separate six-stud stair or continue to the hearth. A rear landing turns onto the loft. Bearing walls, oak joists, posts and a clay gable carry the loft and roof. |
| Bookbinder's house | 100.5 / 286 | A small domestic bindery, with a rear-lit binding bench and press, a front counter and an upper sleeping room. Locals can reach the shop from the east district street. | The shared front yard connects to the timber door. The work and hearth aisles stay separate from the stairs. The rear window lights the bench; the upper windows light the sleeping and storage area. The loft bears on the timber frame and the roof uses slate. |
| Upper Ward manor | -72 / 218.8 | The steward's household. Double-height reception and dining hall, separate kitchen and service entry, private chamber upstairs. The position near the keep suits the household's administrative role. | The south approach branches to the hall door and the kitchen yard. An interior screens passage connects the hall and service wing. A six-stud stair leads to a rear turning landing and the private chamber. Stone plinth, ashlar bearing walls and timber beams support the wing and broad slate roof. Tall hall windows light the public room. Ground and upper service-side windows light the kitchen and chamber. Two rear hearths have separate open flues. |

The buildings' doors and hearths use the existing mechanisms. Rooms are furnished according to use. Closed stair risers and guardrails protect the new lofts and the manor landing. The old build's geometry is available through the separate D2 preview. Later phases deal with the market, dedicated crafting facilities and deterioration.

## Studio inspection

1. Open `outputs/RiftHarvest-CityD3.rbxlx`, press **F5**, and look for `[C9 RESULT]`, `[D1 RESULT]`, `[D2 RESULT]` and `[D3 RESULT]` in **Output**. Review the `ResidenceReport` under **Vaeltharyn Residential Districts**.
2. Walk from each district street into its yard. Inspect the street setbacks, paved approaches, foundations and roof overhangs. Keep clear of door swing arcs and try each door from both sides.
3. In the west hall house, visit the hearth, pantry, work bay and both upper sleeping bays. In the east ward, visit the loom, binding press and benches, then climb both loft stairs and descend without jumping.
4. Walk from the manor's main entrance through the hall, screens passage and kitchen. Try the kitchen door from the yard. Take the stair to the private chamber and return. Check headroom, guardrails, camera movement, room lighting and room-to-window alignment.
5. Operate every hearth, inspect the open flues and check dusk lighting. With two clients, verify door obstruction behavior and shared state. Return to the fortress through the approved route and recheck streaming as you leave and revisit it.

## Files and validation

- `src/server/CityResidencePlan.luau` describes placements, elevations, entrances, stairs and paving. `src/server/CityResidenceWorks.luau` builds and furnishes the rooms using the existing Timber, Interior and Roof kits.
- `city-residences.project.json` and `preview/city-residences/Boot.server.luau` start D3 independently with the retained D2 and fortress modules. `tests/city-residences.spec.luau`, `tests/CityResidenceAcceptance.luau` and `scripts/check.py` add the D3 checks and source-mapping verification.
- StyLua reached a stable result on pass 2. Selene reported zero errors and warnings. Luau compilation, the repository suites and the D1–D3 plan checks passed. The repository analyzer still reports five existing warnings in the core fixture and TimberKit.
- Rojo built the four places and verified the embedded scripts. Graphify rebuilt with 583 nodes, 1,222 edges and 46 communities.
- Studio runtime and manual acceptance are reserved for the user's inspection. D4 follows D3 approval.
