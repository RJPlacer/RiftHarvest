# Update 19.0 · Vaeltharyn D6–D10

D5 passed the user's Studio inspection. D6 through D10 are cumulative development previews. The integrated D10 place brings the new wards together with the existing city and the accepted C9 fortress at its original coordinates.

| Phase | Purpose, location and circulation | Support and construction |
| --- | --- | --- |
| D6 Cathedral precinct | The cathedral faces the existing processional crossing at X = −179. Its south entry feeds the nave and east sanctuary. A north aisle reaches the sacristy and west choir stair. Across the road, the burial court connects its grave rows to a separate vigil chapel for mourners. | Pier-supported roof ribs, buttressed stone walls and dressed foundations define the cathedral. Side lancets light occupied bays. The choir has a supported stair, deep landing and guardrail. The chapel has room for a vigil table and benches, lit through its end opening. The accepted standalone Last Light Cemetery stays at its existing location. |
| D7 City defenses | West, east and south curtains follow the approved corridors. The South Gate admits carts along the city axis, with controls on both sides, a covered sentry room and a stair to the patrol deck. The northern shoulders stop clear of the C9 meadow and escape route. | Buttressed curtains carry continuous walks that follow the existing grades. Raised gate bars move through a slot just north of the deck. The south wall bridges the D2 culvert on bearing walls clear of its hydraulic opening. Sentry access and wall stairs sit outside the cart passage. |
| D8 Outskirts | The south road continues at the existing grade from Z = 588 to the outer fields. A cross lane joins the farmhouse, threshing barn, well and crop strips. The farmer uses the hearth and pantry. The barn keeps a central handling aisle between threshing and storage. | A continuous supported apron meets the existing road. Timber walls on stone sills carry the farmhouse roof. Load-bearing rafters support the barn roof in removable bays. Gates and tracks are wide enough for cart and on-foot access. |
| D9 Deterioration | Rain entering through a failed barn bay has stained the matching floor and dropped roofing into the old storage stall. Moss follows damp foundations and sheltered wall edges in the precinct. | The separate D8 preview displays the intact barn. D9 removes the failed sections from that completed roof and places corresponding debris out of the handling aisle. Small traces of weathering are outside city routes and probe geometry. |
| D10 Integration | A single preview links farmhouse, gate, market, cathedral, workshop ward and C9 keep. The old northern escape remains reachable. Reports cover earlier phases, city extent, gate and fort controls, and optimization counters. | The optimized preview removes redundant shadow and touch work on selected cosmetic parts. The D9 preview provides a matching baseline. City and fortress collision, raycast geometry and lighting remain available for comparison. |

## Studio walkthrough

1. Open `outputs/RiftHarvest-CityD10.rbxlx` and press **F5**. Verify `[C9 RESULT]` and `[D1 RESULT]` to `[D10 RESULT]` in Output.
2. From the spawn just south of the gate, walk both ways through it. Operate both gate controls, inspect the guardroom, then walk up to the curtain and back. Try to close the gate with a second player standing in its opening and check that the culvert stays clear.
3. Take the cathedral cross street from the market. Check the nave, sanctuary, sacristy and choir stair, then cross to the grave paths and vigil chapel. Recheck the inn's upstairs door controls on the way back.
4. Visit the farmhouse and crops and walk through the barn aisle. Compare the barn with the intact D8 preview. Review lighting at daytime and dusk.
5. Walk from the market to C9. Recheck the old fortress mechanisms and the northern escape, then leave and revisit the new wards to test streaming. Compare D9 and D10 with matching devices, views, lighting and player counts.

## Validation

StyLua stabilized within three passes. Selene reported zero errors or warnings for the final city previews. Repository gameplay checks, Luau compilation, the city plan specification, and all ten city Rojo builds passed. The build verified the exact inherited source mappings, streaming settings and lighting.

| Preview | Local harness passes | Circulation samples |
| --- | ---: | ---: |
| D6 | 15 | 420 |
| D7 | 12 | 3,177 |
| D8 | 10 | 567 |
| D9 | 4 | 39 |
| D10 | 7 | 1,104 |

The isolated geometry harness also confirmed that the South Gate rejects closing on a simulated occupant. Its D10 profile disabled 186 cosmetic shadow casters in the modeled scene. The live preview reports its own counts. Frame rate, actual Roblox collisions, streaming and multiplayer behavior require Studio.

Graphify rebuilt with 666 nodes, 1,392 edges and 51 communities. Its first extraction reported partial parsing of the new kit, defenses and crofts modules. The Luau compiler passed all three. The Studio command-line run exited with code `-1073741819` before producing a playtest result.
