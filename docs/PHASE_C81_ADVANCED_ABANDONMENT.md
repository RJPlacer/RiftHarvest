# C8.1 — Advanced abandonment

Requires installed C8. Adds a separate Rojo preview; no existing source files are replaced. Uses original C8 ruin pass and then a second deterministic visual pass before the retained C7/C8 route and mechanism checks. No gameplay changes to gates, doors, hearths, stairs, flues or ancestral stones.

- Five localized curtain/crown damage areas: more merlons/caps removed; irregular masonry remnants at original bases. Continuous parapet breastwork remains intact. Surface fissures are cosmetic, not structural simulation.
- Selected Gothic and service windows have contiguous missing glazing with ragged remnants and missing leadwork. Original glass collision remains invisible for safety.
- Broken bench/table/shelf boards, torn mattresses and textiles, fractured throne back and upper crate remnants. Original furniture collision/counts remain unchanged; no inventory changes. Debris is grounded by raycasts.
- Broader ivy leaves and stems placed only after a solid masonry raycast. Moss mats and weeds require a ground hit at the intended elevation. Growth concentrates along outer walls, tower bases and selected exposed building walls.
- All new details are anchored and noncolliding/nonqueryable. Additional decorative part count is reported; profiling on device remains required. No new lights or custom mesh assets.

Build fortress-ruins-advanced.project.json; run in Studio and inspect [C8.1 RESULT], AcceptanceReport, and the C8.1 Advanced abandonment details folder. Verify prior routes, gate controls, relightable hearths and day/night control. Manually inspect damage from outside and from inside. The automated checks measure generated pieces and placement samples, not artistic quality. Existing C8 and C7 previews remain separate.
