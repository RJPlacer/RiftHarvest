# Phase B2 — Gothic openings

Separate local preview; no existing game, cemetery or masonry files changed. Requires B1 or B1.1 MasonryKit and renderer. B1.1 preferred.

Build: `.\.tools\rojo.exe build openings-preview.project.json -o build/RiftHarvest-OpeningsB2.rbxlx`. Press F5. All four samples face the spawn; positions X -60, -20, 20, 60, Z -12.

- Station 1: walk through pointed arch; inspect staggered voussoirs and jambs.
- Station 2: inspect open quatrefoil and mullions; the window has an invisible lower-opening barrier.
- Station 3: use E at door control to open and close both leaves, then walk through. Step away from swept area before closing.
- Station 4: use E by gate control; verify closed barrier and raised passage. Step out of gate area before lowering. Moving models use instantaneous poses, not continuous animated motion.
- Verify both directions of traversal, no clipping, visible stone joints, and both front/rear views.
- Client Output should report B2 templates 2/2, rendered 5/5, fallback 0 (once replicated); floor probe failures should be 0/12. Native collision proxies are approximate, not exact mesh collision.

This is a Studio-only visual test with EditableMesh overlays; fallback geometry remains visible if mesh creation fails. No live game integration or mobile performance acceptance yet.
