B6 lint fix: use riftharvest_kingdom_190_phaseB6_fixed.py instead of the original installer. All validation remains enabled. Only three unused loop variables were renamed.

# Phase B6 — Purpose-driven ruined residence

The separate `ruin-preview.project.json` compares the accepted B5.1 family residence (left) with the same house after prolonged abandonment (right). The production kingdom and the B5.1 preview are unchanged. Design assumption: localized failure of the front-right roof bay after long neglect; no fire or attack is implied.

- The roof opening removes shingles and divides the original collision deck and affected rafters. Three normal-direction raycasts inspect the opening. The intact roof and remaining structural frame are retained.
- The former occupants are recognizable from the surviving beds, dining area, pantry and fireplace. Darker damp plaster and timber, missing dishes and nearby fallen roof debris indicate neglect.
- The abandoned hearth is off and its interaction disabled. The main entrance remains usable. Small debris is intentionally non-colliding; structural floors, remaining roof, stairs and guards keep their original collision.
- This is a single, moderately damaged residential variant, not a dynamic structural simulation. No randomized destruction of access routes or live gameplay economy is introduced. Severe ruins, other building types and terrain integration remain future work.

## Acceptance in Studio
1. Run both houses in Play mode. Inspect roof from above: the right-hand opening must show daylight through the deck, not a solid hidden surface. Output should report 0/3 blocked roof opening probes.
2. Enter both homes, ascend the single stair and cross the gallery into both sleeping areas without jumping. Check camera clearance and railings.
3. Confirm the intact hearth works, the ruined hearth stays off, and the chimney still corresponds to its firebox.
4. Verify debris remains grounded and near the damaged roof bay; no obstructed doors, floating fragments, unsupported-looking roof sections or new runtime errors.
5. Inspect part count before city integration. This workshop deliberately shows two full-detail houses; it is not a city performance benchmark.
