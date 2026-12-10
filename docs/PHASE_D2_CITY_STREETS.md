# Update 19.0 · D2 Vaeltharyn streets and public works

The user reported all D1 Studio inspection items passed. D2 develops the streets and public infrastructure in a separate Rojo preview. The accepted fortress and approved road graph, plot envelopes, spawn, levels and escape routes inform all construction.

## Purpose, circulation and construction

| Work | Users and location | Circulation and support |
|---|---|---|
| Royal approach and Gate Street | Carts and travelers between the keep, market and future South Gate | Cobbled load-bearing road from Z=129. Mixed stone courses at the sides remain flush with the full 22-stud route. The keep apron stays intact. |
| District streets and frontages | Neighbors, vendors and visitors on the two terrace loops, cathedral cross street and building approaches | Stone on busy streets, compact gravel beside workshops, rougher surfaces in the two 8-stud alleys. Finished thresholds meet the approved grades. Royal, district and service lanes remain clear of fixtures. |
| Market and hitch rail | Market customers and merchants tying up pack animals on the east market margin | The crossing stays open north–south and east–west. A rail on paired stone sockets serves the eastern holding area on level paving, outside both crossings. The planned stall space stays open. |
| Public cistern court | Residents collect water from the south entry on the merchant cross street | Approach at X=93 leads into a paved court with room to pass either side of the trough. A sealed raised reservoir drains through a gravity spout into an open stone trough. The solid plinth carries the reservoir and the cap closes its maintenance opening. Players operate the draw tap at the trough. No playable interior is needed for this sealed utility. |
| Eastern waterworks | Maintenance workers reach the ditch crossing near the workshops and the settling basin from the existing maintenance lane | An open cut in the accepted easement falls south, bends into the lower basin and leaves through a covered culvert beneath the future wall line. Stone sills protect the trench edges. The maintenance crossing spans the ditch and bears on the banks. Basin rails protect the approach. The culvert has real headroom for water and an opening at both ends. It is a drain, with no avatar route through it. Future wall foundations will need to preserve the culvert. |
| Street lights | Visitors walking between the high ward, market crossing and public cistern | Three shielded lanterns mark these destinations. Posts carry the brackets and sit outside circulation. The western and northern escape remains unlit. |

Runoff is kept away from the public water supply and the fortress cellars. The eastern trench is dry in this preview, with a graded invert and a real cross section for water to follow. The tap runs independently, with no inventory effect. The city wall, houses, cathedral and market stalls remain reserved for their respective phases.

## Inspection route

1. Open `outputs/RiftHarvest-CityD2.rbxlx` in Roblox Studio and press **F5**. Verify that the local server prints `[C9 RESULT]`, `[D1 RESULT]` and `[D2 RESULT]` with zero failures.
2. Walk from the south apron along the cobbled road to the fortress and back. Walk through the market in both directions, turn at street junctions and traverse both rough-surfaced alleys. Check the clear frontages, material changes and grade transitions.
3. Enter the public cistern court from the merchant cross street. Walk past both sides of the trough and use **Draw water** at the south lip. Confirm the temporary stream appears, the tap returns to idle and two clients see the same state.
4. From the workshop delivery road, cross the drainage ditch and return. Follow the western ditch bank to the basin and inspect the rail, visible basin floor, culvert mouth and open outfall. Review slopes and cycle through a night inspection via local `Lighting.ClockTime`.
5. Recheck the fortress entry, northern escape, nearby streaming and retained interactions. Report visual issues or traversal problems before opening D3.

## Validation

| Check | Result |
|---|---|
| StyLua, Selene and Luau | Formatting reached stable bytes on pass 3. Format check, lint and compilation passed. The existing shared-code analyzer warnings remain in core test fixtures and TimberKit. |
| Layout, repository suites and Rojo | Existing suites and D1/D2 plan tests passed. The D1 and D2 previews built successfully. Their place XML matched the exact source mappings, and D2 uses the same C9 dependencies, streaming settings and global lighting. |
| Graphify | Rebuilt successfully with 559 nodes, 1,154 edges and 37 communities. |
| C9 in D2 Studio | 190 pass / 0 fail. |
| D1 regression in D2 Studio | 52 pass / 0 fail, including 3,091 surface probes across 877 city ground parts. |
| D2 in Studio | 22 pass / 0 fail, including 21 drainage samples. |
| Additional single-client Studio checks | The client prompt triggered the draw cycle and returned to idle after four seconds. A test avatar crossed the ditch bridge in both directions. Three public-works lights enabled at 21:00. |

The user approved proceeding to D3 based on these D2 Studio results. A separate user walkthrough and two-client session were not reported.
