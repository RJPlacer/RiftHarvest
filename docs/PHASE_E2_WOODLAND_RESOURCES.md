# Update 19.0 — E2 Woodland, river and cave resources

Baseline: RJPlacer/RiftHarvest commit 5242c19. This is the E2 milestone in the committed `docs/PHASE_E_F_WORLD_ROADMAP.md` (not the earlier proposed ten-stage roadmap).

E2 reuses the accepted E1 voxel allocation, city, fortress, river bridge and cave. No voxel writes beyond E1, no changes to city/fortress geometry, no changes to the playable legacy world. It enriches the western woodland (X -256..-106, Z 1060..1290). Existing simple E1 trees at eligible sites are replaced in the E2 preview only after exactly one original trunk and three original crowns are identified and the new tree is grounded. Other E1 trees and reeds remain. Additional tree sites respect all existing E1 sites, terrain grade, paths, water, cave, signs and future reserves. A glade excludes new trees; existing E1 trees are retained or upgraded. The existing E1 tree count attribute records E1's original count; the E2 model records replacement and additional counts separately.

- Three planned forms: Riverwood, oak and Scots pine, with branch skeletons, varied irregular foliage, rooted flares, fern clumps, capped fungi and decaying logs. Actual species/counts depend on successful surface raycasts.
- Grass/sedge clumps on dry river margins, avoiding the bridge and roads. E1 retains the original water body, route, supported crossing and wetland margin.
- Exposed iron on raycast-verified mine walls, not ground pickups; only if the wall is at least 6.1 studs from the sampled passage center. Low-cost survey lamps at eligible seams. No cave terrain modifications.
- Geometry budget: up to 60 upgraded/new trees (at most 36 additional), 3,400 added parts including river and mine details. Decorative pieces are anchored, noncolliding, non-touching; living lower trunks have collision; ore targets are queryable. Roots and log endpoints use actual terrain samples. Actual counts in `[E2 WOODLAND]`.
- `RegionalE2Works.nodes(root)` returns the existing GameService node descriptor shape (`part`, `item`, `gatherKind`, `personal`, `safe`, `ready`, `cooldown`). The `Riverwood`/`Wood` 25s and `Iron`/`Ore` 35s conventions match `ResourceLandscape.luau`. All tree species yield the existing generic Riverwood item in that convention. Mushrooms are cosmetic; no new item ID is invented. E2 is an environment preview, not a connected profile session. No reward grant, prompts, new save data, or cooldown enforcement is installed here; bind descriptors to the existing authoritative gathering service during F2. Do not treat a node descriptor as a completed harvest transaction.

## Validation

Installer checks the commit-pinned inherited mapped source, writes all new code in a temporary stage, runs StyLua to convergence, Selene, Luau compile, E1 and E2 pure specs, Rojo and exact embedded-source comparison, before installing. The installer appends an E2 check to `scripts/check.py` (only if the committed baseline is unchanged or it is already the identical E2 version). Original E1 project and boot are untouched. The E2 boot runs the E1 checks after the forest, river and ore build, followed by E2 acceptance, before enabling the inspection spawn. D10 startup checks are inherited. Run `python scripts/check.py` for full regression and `python scripts/graphify.py build` locally. Studio tests are required; actual FPS, tree counts, ore count and geometry appearance cannot be asserted from static checks.

## Studio inspection

1. Open `outputs/RiftHarvest-RegionalE2.rbxlx`, F5. Verify `[D10 RESULT]`, `[E1 RESULT]` and `[E2 RESULT]` with zero failures, and `[E2 ARRIVAL]`. Record `[E2 WOODLAND]` counts.
2. Follow woodland loop from the junction. Inspect the tree silhouettes, roots at slopes, natural spacing, fern and mushroom clusters, logs, and open walkable shoulders. Look for intersecting foliage/objects or floating roots. Check paths in both directions; shrine and future reserves remain usable.
3. Walk the bridge in both directions and inspect the bank vegetation and water. Visit wetland margin; confirm shoreline and river flow appearance are unchanged.
4. Enter the mine, inspect the iron-bearing walls and lanterns, reach every seam and return. Seams are environment targets, not interactive inventory grants in this preview.
5. Revisit crofts, city gates and the fortress, including underground and escape routes. Check dusk lighting and streaming; repeat with two clients and representative mobile graphics settings. No change to streaming settings or global lighting.
6. E3 follows only after manual acceptance. E3 in the committed roadmap is the first infested expedition, not the earlier proposed mountains-only stage.
