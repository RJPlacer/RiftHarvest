# C6 Fortress Service Buildings

C6 occupies the four original C5 room reservations: Barracks (-64,28), Armory (-64,-12), Kitchens (64,28), Stores (64,-12). Each building is 40 x 32 studs; local +X faces the courtyard. All main floors are at grade. The nine-stud entrance and six-stud central aisle remain usable. The C5 gatehouse, towers, citadel and their acceptance routes are inherited without edits. Roof eaves Y=11 and ridge Y=17.

- Barracks: eight beds and eight interactive visual chest lids, with a central circulation route.
- Armory: working double doors, two approach controls, occupant check before moving, barred windows, weapon racks and inspection table. Doors start open and are not faction-restricted.
- Kitchens: preparation/serving tables, pantry and water barrels, connected firebox and open chimney (outlet Y=20.5), fire/light/smoke toggle, hanging decorative cauldron. The flue is outside the roof edge.
- Stores: provision shelving, six barrels, ten crates and grain sacks.
- Glazing on non-armory buildings, supported gabled slate roofs, real stone walls and lanterns. Windows and doors align with interior use.

## Verification
Run the installer dry run and installation, then build fortress-services.project.json and press F5. Read [C6 RESULT], then manually walk the entrances and aisles, open/close both sides of the armory doors, test occupancy protection, toggle the kitchen fire, inspect the chest lids, check all previous C5 routes and look for floating or intersecting parts. No cooking, equipment, inventory, sleeping or economy gameplay has been added; the furnishings are primarily environmental. The smoke is a visual effect. Check actual part counts and performance; optimization is C9.
