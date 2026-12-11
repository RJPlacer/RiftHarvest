# Update 19.0 · D4 Vaeltharyn market ward

The user approved the D3 Studio inspection. D4 develops the market square, merchant hall, inn and stable in an isolated preview at the lower terrace grade of Y = -4. X is east and +Z is south.

| Site | Occupants and purpose | Circulation, support and openings |
| --- | --- | --- |
| Market square, X −31 to 31, Z 410 to 463 | Produce sellers, cloth merchants and potters trade near the public road crossing. | Stalls face the cart axis from the outer pockets. The 22-stud north–south axis, 14-stud cross street and D2 hitching point remain usable. Counters face customers, stock stays behind each counter, and timber uprights carry the fabric roofs. |
| Merchant hall, centered at (76, 461.5) | A weighmaster and clerk receive goods, assess weights and keep a ledger. | Visitors enter from the north. The east cart court feeds a wide door into the stockroom. Goods reach the hall through a broad passage. The scale and desk sit beside daylight openings. A stone plinth supports the framed walls and slate roof. |
| Inn, centered at (−68.5, 461.75) | The innkeeper serves meals and beds to traders. | The north entry leads to the common room. The south door serves the kitchen from the yard. A six-stud stair reaches a turning landing and a lodging corridor. The west guest room spans the south side and the east room extends to the north wall. Each has a sliding door and a clear path to its bed. Oak joists carry the upper floor. The west hearth serves the kitchen through a connected exterior flue. |
| Stable, centered at (−97.5, 457.75) | A groom waters and feeds pack animals away from the inn's public entrance. | The west service street opens into the south-facing yard. Both bays face the yard, with a feed trough at the back and a low divider between bays. Timber posts and dressed stone pads carry the roof. |

The preview depicts an intact market ward. Trading and lodging transactions are outside this phase.

## Studio inspection

1. Open `outputs/RiftHarvest-CityD4.rbxlx` and press **F5**. Check Output for `[C9 RESULT]` and `[D1 RESULT]` through `[D4 RESULT]`. The `MarketReport` records the D4 probe outcomes.
2. Walk both market axes from end to end. Approach each counter and the existing hitching rail. Verify the canopies, civic lighting and street transitions at eye level.
3. Enter the merchant hall from the cross street. Visit the weighing table and ledger desk, then walk through the stockroom and its east door to the cart court.
4. Enter the inn from the north, reach the tables and hearth, and exit to the south yard. Walk the stable route to the west service street and into both bays. Climb the inn stairs and visit both guest rooms. Close each door from inside, reopen it and walk back to the landing without jumping.
5. Inspect the roof, flue, window light and foundations. With two clients, exercise obstruction and shared state on the doors and hearth. Revisit the residences and fortress to verify traversal and streaming.

## Validation

- StyLua stabilized on pass 2. Selene reported zero errors and warnings. Luau compilation, the gameplay suites and the four city plan specifications passed. Rojo built the default place and four city previews and verified their embedded source mappings.
- A temporary Luau geometry harness reported 39 D4 passes and zero failures across 915 floor and clearance samples. It modeled anchored part bounds and raycasts. Roblox collision, replication, lighting and avatar traversal still need Studio inspection.
- Graphify rebuilt with 605 nodes, 1,295 edges and 39 communities. It reported partial extraction of `CityMarketWorks.luau`. The Luau compiler passed that file.
- The Studio command-line run exited with code `-1073741819` before producing runtime results. D4 awaits the user's Studio inspection before D5.

## Inn circulation fix

Studio inspection exposed a trap when the east guest door blocked its own opening from inside. The west room now uses the south wing and the east room occupies the full depth of the loft east of the divider. Both 5.4-stud doorways have wall-mounted sliding leaves and controls on both sides. An occupied threshold blocks closing.

The revised local geometry harness passed 41 D4 checks across 969 samples and exercised opening from inside and occupied-threshold closing for both guest doors. Real avatar movement and two-client door behavior await Studio reinspection.
