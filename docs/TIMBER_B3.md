# B3.2 — Wealden timber house prototype

Standalone preview only: `timber-preview.project.json`. The accepted kingdom is not modified.

The house uses a three-bay arrangement with a recessed double-height hall, two jettied end bays, a continuous flying wall plate, exposed timber framing, lime-plaster-inspired infill, mullioned windows, and a temporary continuous pitched roof. The native geometry is intended to be reusable without EditableMesh allocations. Reuses MasonryKit for stone foundation walls; no Gothic entrance is forced onto a domestic house. Native masonry fallback is deliberately retained in this standalone preview.

All dimensions are in studs, local +Z is the entrance side. Ground floor 0.7, upper floor 9.4, fourteen treads per staircase (0.6214 rise, 0.836 run), tread width 6.0. Walk both stairs and return; check landing/guard rail clearance. For door operation, stand clear of the threshold and the outward swing, then press E at either approach. The oak door changes poses without animation. Window guards prevent falling from upper openings. B3.1: open treads with twin stringers, sloping handrails, a 2.8-stud rear landing (previously 2.2), a 3.8-stud upper front recess (previously 2.6), fitted window surrounds, timber pegs and stronger jetty brackets. B3.2 expands the rear wall from Z=-8 to Z=-13.2; ground depth is now 21.2 studs. Front elevation width, entry and jetty are retained. Stair starts at Z=3, ends at Z=-8.7, giving 5 studs gross lower approach and 4.5 studs gross upper landing. Stairwell width 6.4; nominal rail clearance 5.96 studs. Gallery strips are 2.8 studs gross, for single-file movement. Eave is 18.2 and temporary roof follows the new depth. Floor/headroom probes sample the expanded approaches and approximately 8 studs of vertical clearance. These are design dimensions, not a runtime guarantee. No furniture or detailed roof tiles are included until B4/B5.

Historical inspiration: https://www.vernacularbuildingglossary.org.uk/a-z/wealden-house/ . Game-scale approximation, not a reconstruction of a specific historic building.

## Acceptance
- Enter/exit and close door from both sides (step clear of swing).
- Walk through central hall to both end bays.
- Ascend and descend each staircase without jumping or clipping.
- Check both upper floors, guardrails and landing access.
- Check exterior jetty supports, continuous eaves and roof closure.
- Inspect output: floor and headroom probe failure counts should both be zero. These are discrete ray samples, not a replacement for traversal.
- Verify main kingdom remains unchanged.

## B4 roof refinement
The temporary roof was replaced in the same workshop by `RoofKit.gable` with a 45-degree pitch, 1.15-stud front/rear overhang, 1.3-stud end overhang, overlapping staggered clay-colored slate-material shingles, oak rafters, fascias, bargeboards and round ridge caps. Continuous native decks own collision; cosmetic detail does not. The roof module supports `clay`, `slate`, and `wood` palettes and a broad-course low-detail mode, not yet visually accepted. The external capped masonry chimney is grounded and decorative; it is not a functional hearth or flue. Dormers are deferred until roof penetrations can be tested. B3.2 stairs and probes are retained. The main kingdom is not edited.

Inspect all four elevations, the roof from above, gable closure, chimney base, rafters from inside, and both stairs. Verify B4 output, floor/headroom probes, and no runtime errors. Test door again. Individual tiles are workshop high detail, not yet intended for every city house.
