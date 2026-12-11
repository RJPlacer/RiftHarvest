# Update 19.0 · D5 Vaeltharyn workshops

The D4 inn circulation fix carries forward. D5 develops the approved Workshop Ward site at X 166–211, Z 451–474 and Y = −4. Its south service approach joins the existing delivery street at X = 194.

| Space | Users and work | Circulation, structure and daylight |
| --- | --- | --- |
| West smithy | A smith and apprentice take stock from the fuel and blank shelves to the forge, anvil and quench trough. | The stone bay has its own south door and a work aisle west of the anvil. A real flue draws from the west firebox. Stone walls carry the slate roof and a high north window lights the anvil. |
| East joinery | A woodworker makes handles, crates and building fittings. Local traders collect finished work from the service yard. | A masonry division keeps the timber stock away from the forge. The east bay has its own south door, a supported workbench and vise in the daylight from the north and east. A free aisle runs past the stock shelves. |
| Shared service court | Carts unload charcoal, iron blanks and boards from the south road. Smiths quench work in the west corner and carry fittings across the yard to joinery. | The flush paving links both doors without narrowing the delivery street. The trough and fuel bin stay at the western edge. An exterior flue and the open court keep the work areas ventilated. |

The forge, anvil and quench trough support a shared demonstration for a small hinge fitting. Operate the forge, heat the blank with **F**, then work it at the anvil and quench it at the trough with **E**. The sample stays at the station. The joiner's vise opens and closes independently.

## Studio inspection

1. Open `outputs/RiftHarvest-CityD5.rbxlx` and press **F5**. Look for `[C9 RESULT]` and `[D1 RESULT]` through `[D5 RESULT]` in Output.
2. Follow the delivery street to the workshop court. Check that both doors open from either side, the thresholds are flush and the forge aisle stays clear.
3. Work through the fitting sequence and reset it. Try the forge prompt while the hearth is cold. Inspect the firebox, flue, bellows, anvil and water trough.
4. Enter the joinery, pass the timber rack, and operate the vise. With two clients, check that both see the same forge progress, door states and vise position. Leave the area and return to check streaming.
5. Revisit the D4 inn, close and reopen both sliding doors from inside, then walk back to the landing. Repeat the fortress and waterworks routes through the inherited city preview.

## Validation

- StyLua stabilized on pass 2. Selene, Luau compilation, repository gameplay suites and all five city plans passed. Rojo built the D5 preview and verified its embedded source and inherited module mappings.
- A temporary Luau geometry harness passed all 18 D5 checks across 213 circulation samples. It also confirmed that the station rejects heating with a cold hearth and rejects a second heat action while work is underway.
- Graphify rebuilt with 615 nodes, 1,294 edges and 48 communities. Roblox rendering, actual character traversal and two-client replication still need Studio inspection.
