# Update 19.0 · D1 Vaeltharyn city master plan

D1 establishes a walkable site for the fallen capital and reserves space for future construction. The inspection build is `outputs/RiftHarvest-CityD1.rbxlx`. The site and reservations are editable in `src/server/CityPlan.luau`.

## Repository preflight

- The local `main` and its cached `origin/main` pointed to `ee878e4` (B1–B2). The accepted later-phase projects and source were already present in the working tree, including local changes to MasonryKit and OpeningKit. All nine C9 modules initially matched the source embedded in both existing C9 place files. Both C9 projects use the accepted cold kit variants. The current checkout is `E:\RiftHarvest`. The older README still names a C: drive path.
- The repo's pinned RTK executable and `rg` were unavailable. The full checks ran directly with the installed executables. The initial check passed with pre-existing Luau analyzer warnings in `tests/core.spec.luau` (three shadowed names) and `src/server/TimberKit.luau` (two insert positions).
- The C9 south route paint ends at Z=116 and the supported meadow ends at Z=129. The intervening 13 studs form a grass apron between C9 and the new road. The escape stair begins at (0, -151) and has a fixed privacy screen at Z=-156. The exterior passage bends around the screen before it reaches the new meadow.

## Site and streets

Coordinates are X east, +Z south, Y up, in studs. The city occupies X=-242..242, Z=129..588. A separate northern meadow and two side shoulders meet the existing C9 ground at grade. The entire C9 volume at X=-132..132, Z=-160..129 stays reserved at all heights. The city has its own afternoon lighting and shares C9's streaming settings (64-stud minimum and 192-stud target).

| Place or corridor | X/Z coordinates | Grade / width | Purpose |
|---|---|---|---|
| Royal and trade axis | X=0, Z=129..584 | 22 studs wide | C9 approach, public square and future South Gate share one cart route. |
| Upper cross street | X=-126..138, Z=250 | Y=6, 14 wide | Connects the Upper Ward to the west and east neighborhoods. |
| District streets | X=-126 and 138, Z=250..436 | 14 wide | Vertical connections between upper housing and lower civic uses. |
| Market and cathedral cross street | X=-215..138, Z=436 | Y=-4, 14 wide | Links the cathedral precinct, market and merchants. |
| Rear service streets | X=-126..206, Z=484 with links back to Z=436 | Y=-4, 12 wide | Keeps workshop delivery traffic out of the market crossing. |
| Future alleys and maintenance lane | West X=-194..-126 and east X=138..210 at Z=288. Southward lane at X=206, Z=484..534 | 8 wide | Provides local access, rear circulation and access for drainage maintenance. |
| Protected western verge | From (-13,-160) via (-13,-194), (-156,-194) and (-156,170) to the west upper cross street | 8 wide | Quiet maintenance and escape route outside C9's reserved volume. |
| South arrival | X=-18, Z=573 | Y=-10 | Spawn on the south apron clear of the main cart lane. |

Grade bands are Y=0 through Z=151, Y=6 at Z=197..310, Y=-4 at Z=390..502 and Y=-10 from Z=550. Continuous ramps connect them, with the steepest at about 13%. The foothold beneath each ramp is solid. Temporary color markings follow the actual grade and have no collision, raycast or touch behavior. The market and streets use temporary compacted ground surfaces. The higher civic terrace keeps noble and residential plots close to the keep. The lower cross street connects the cathedral, trade and workshop districts across the slope.

## Plot and infrastructure reservations

| Reservation | X bounds | Z bounds | Grade | Access / interior-first brief |
|---|---:|---:|---:|---|
| Noble estate | -105..-35 | 204..235 | 6 | South from upper cross street. Household hall, separate service yard, kitchens and stair. |
| West family houses | -110..-55 | 273..305 | 6 | West from district street. Street doors, hearth halls, sleeping lofts and rear courts. |
| East artisan homes | 52..120 | 270..306 | 6 | East from district street. Ground-floor workrooms with direct street access, family rooms and stairs clear of work traffic. |
| Market square | -31..31 | 410..463 | -4 | Public crossing stays open along the trade axis and transverse streets. Leave stall space around the crossing. |
| Inn and stable yard | -108..-47 | 451..473 | -4 | West off the market service street. Common room and lodging stair with a separate service door and yard for animals. |
| Merchant hall | 42..112 | 450..473 | -4 | East off the market service street. Weighing and trade floor, stockroom and cart apron. |
| Public cistern court | 75..111 | 398..423 | -4 | From the cross street on the south. Reserve covered storage, a clear public collection court and maintenance access. |
| Cathedral and burial ground | -215..-150 | 391..424 and 447..497 | -4 | Public procession crosses the cathedral road between the two sites. Preserve room for nave, aisles, sacristy, stair and outdoor paths. The reservation is for the capital's precinct. Existing accepted cemetery geometry has its own project scope. |
| Smithy and workshops | 166..211 | 451..474 | -4 | South from the service street. Fire, smoke, fuel delivery and quenching occupy an outer yard away from dense housing. Plan a ventilated forge bay and separate storage. |
| Drainage and settling basin | 220..230 and 169..220 | 398..543 and 538..550 | -4 down to -10 | Downhill eastern easement meets the basin inside the south wall line. Maintenance lane approaches from the north. Reserve a future culvert through the wall and keep the public cistern separate from runoff. |
| Curtain and South Gate | West X=-238..-228, east X=232..242 along Z=149..550. Southern band Z=550..562 with gate opening X=-15..15. | See alignment | Varies | Wall shoulders stay south of the keep and clear of the western path. Preserve guard space, access to the wall walk and carts' outward route at the gate. |

The river and bridge remain undecided. D1 uses a dry drainage reservation because the south-facing slope already provides a plausible water route without excavating near the fortress. Layout, grades, lighting, reservation envelopes and road widths are D1 design choices. Building rooms, foundations, daylight, roof and chimney supports are later design work. The existing C9 fortress stays at the original coordinates, including chambers, stairs, portcullis, hearths and ruin details.

## Launch and inspect

1. Open `E:\RiftHarvest\outputs\RiftHarvest-CityD1.rbxlx` in Roblox Studio and press **F5**. The edit viewport starts empty because Luau constructs the preview at runtime. To rebuild, run `python scripts/check.py` from `E:\RiftHarvest`.
2. Open **Output**. Verify zero failures on both `[C9 RESULT]` and `[D1 RESULT]`. Inspect Workspace → Vaeltharyn City Master Plan → AcceptanceReport for per-route checks, surface sample counts and readiness.
3. From the South Road arrival, walk north through the future gate, market and upper ward to the keep. Repeat in reverse without jumping. Walk both sides of each grade change and the grass apron at C9. Review junction widths and turns at ground level.
4. Walk the west and east neighborhood loops, each future alley, the cathedral–burial-ground crossing and the workshop delivery and maintenance routes. Compare the plot frontages with the map. Confirm signs and outlines never catch an avatar or block a sightline ray.
5. Enter the fortress through the main gate. Inspect wall walks, rooms, ruin details, overgrowth and roof breaks. Test both fireplaces, chest, both portcullis controls, armory and underground doors. Walk each stair shaft, chamber and the north escape. Turn west around the screen, follow the meadow to the verge and return to the city along the western flank.
6. Use a local server with two players. Exercise gate and door obstruction behavior and state synchronization. Leave the fortress toward the south apron and along the north verge, then revisit it to check streaming. Review visual continuity and runtime behavior in both directions. Use `Lighting.ClockTime` in the local preview to inspect night conditions.
7. Approve D1 after the manual inspection. D2 depends on that approval.

## Validation results

| Check | Result |
|---|---|
| StyLua | Reached a byte-stable result on pass 2 for changed Luau. The final format check passed. |
| Selene and Luau | Zero Selene errors, warnings or parse errors for both source and preview mappings. Luau compilation passed. The repository analyzer still reports the five pre-existing warnings listed in preflight. |
| Repository suites | 227 core, 16 stamina, 210 mock-engine and 14 mock-cloud checks passed. D1 also passed the grade, road connectivity and 19-reservation layout checks. |
| Rojo | The default and D1 places built successfully. D1's place XML contains exactly its mapped scripts and the same nine C9 dependency mappings. |
| Graphify | Rebuilt successfully with 543 nodes, 1,115 edges and 44 communities. Its partial Luau extractor reported an error region in FortressWorld. The Luau compiler and actual Studio execution verified that module. |
| Studio Play | C9 reported 190 pass / 0 fail. D1 reported 52 pass / 0 fail from 3,091 surface probes across a city build with 252 ground parts. The player arrived on the south apron. The user subsequently confirmed all D1 Studio inspection items passed. |

The untouched standalone C9 place and the first D1 integration run both reported 185 pass / 5 fail under Studio 0.750.0.7502041. Studio diagnostics confirmed solid floors at the correct elevations and exactly 8 studs to two gatehouse headers and three underground lintels. The old clearance ray started 0.15 studs above the floor and went up another 8 studs, so it treated those valid thresholds as blocked. The shared C9 probe now checks the hit height relative to the actual floor datum. The fortress geometry, collision, mechanisms and saved C9 comparison builds are preserved.
