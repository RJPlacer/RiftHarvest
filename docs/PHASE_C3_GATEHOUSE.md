# C3 — Functional south gatehouse
Derived from corrected C2. Independent preview; no earlier source modified.

- South curtain shortened to meet 84 x 40 stud gatehouse; central passage 24 studs wide, nominal arch clearance 9–11.2 studs.
- Guardrooms flank entrance. One west staircase (24 half-stud rises) reaches upper operating chamber. East/west wall walks connect at elevation 12. West side bypasses stair aperture at its south end.
- Gate initially raised. E at upper winch or protected east guardroom lever toggles it. Grille travels 12 studs into upper room; raised position concealed from outside. Chain/drum are simplified visual approximations, not physics constraints. Closed invisible collision panel prevents squeezing through bars. Collision is disabled during motion; occupancy checks stop/reopen a closing gate if a humanoid is in the threshold. Not a production security system or damage mechanic.
- Guards around stair aperture and gate slot. Roof is not an accessible fighting platform in this phase. No production world integration, enemy AI, authorization or damage mechanics yet.

Run installer dry-run, install, graphify, build `fortress-gatehouse.project.json`, then F5. Check `[C3 RESULT]` and manually walk ground guardrooms, west stairs, upper bypass, east and west battlements. Toggle gate from both controls; verify closed gate blocks passage and open gate clears it; test occupancy with another avatar in multiplayer Studio. Inspect slot and clearances. Existing C2 checks retained where applicable. Geometry probes do not substitute for actual avatar testing.
