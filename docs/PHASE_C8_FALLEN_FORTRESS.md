# C8 — Fallen fortress: structural deterioration and environmental storytelling

The accepted C7 preview remains intact. C8 builds its own copy and applies a deterministic ruin pass before the C7 acceptance probes. The assumed history is prolonged abandonment and localized roof failure, not uniform destruction. No new gameplay, loot, faction or portal mechanics are implied.

## Damage plan
- Barracks: south roof leak, partial collapse over sleeping area, damaged blankets, slate and timber debris.
- Storehouse: north roof failure over provisions, worn crates and barrels, slate and timber debris.
- Great Hall: localized east roof collapse, broken glazing, torn standards, weathered throne, fallen slate. Royal and council stairs remain intact.
- Curtain walls and NW tower: missing upper merlons/caps, chipped facing and debris below; continuous protective breastwork retained.
- Gatehouse and watchtowers: weathered stone, worn benches and empty racks; no damage to moving gate, controls, floors, stair treads or guide tracks.
- Kitchen and royal bedroom: cold but relightable hearths, soot and broken pottery; flues and chimney structure preserved.
- Underground: damp stone and moss, depleted furnishings; actual ceilings, door mechanisms and stair openings retained.
- Six ancestral stones, plus a day/night inspection prompt near the south spawn. No portal gameplay.

Roof deck, tile and rafter pieces are clipped against bounded world-space rectangles; adjoining solid roof pieces remain. Broken panes retain invisible safety collision; rubble, plants and chips are anchored noncolliding. Masonry damage is facing-only except missing upper merlons; this is not a structural physics simulation. Furniture damage uses shortening, weathering and missing decorative objects; structural furniture cores and inventory counts are retained. C8's two private preview modules differ from C5/C6 only in the initial hearth state. Do not alter original C7 source to install this variant.

## Verify
Run the installer with --dry-run and then without it. Build fortress-ruins.project.json and play. Check [C8 RESULT] in Output and the AcceptanceReport. Inspect three roof holes from above and below, verify light/fire prompts, gate controls, stair routes, prison cells and escape tunnel. Day/night control is near the south spawn. Run scripts/check.py for wider project validation. Runtime and visual acceptance on the actual Roblox client remain required.
