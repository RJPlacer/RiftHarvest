# RiftHarvest — Codex development handoff

## Starting point

Continue the existing Roblox/Luau project at `E:\RiftHarvest` (Windows PowerShell). Repository: `https://github.com/RJPlacer/RiftHarvest`, branch normally `main`. Work in the actual local repository; do not generate another Python installer unless requested. Do not assume the remote has all the locally installed changes. Inspect `git status --short`, `git log -1 --oneline`, the project tree, existing `AGENTS.md` and project validation scripts before editing. Do not reset, clean, discard, commit or push unrelated work. Do not push unless the user explicitly authorizes it.

The user confirmed completion of phases A-D. E1 extends the accepted D10 city from the croft road at Z=740 in a separate regional preview. See [the E1 regional plan and Studio checklist](docs/PHASE_E1_REGIONAL_TERRAIN.md). The [E and F roadmap](docs/PHASE_E_F_WORLD_ROADMAP.md) lists later milestones. E2 follows the user's E1 Studio inspection.

Phases A (cemetery/Gothic environment), B (medieval residential architecture) and C (royal fortress) are accepted by the user's Studio inspections. C9 passed all 13 manual criteria, including streaming, multiplayer mechanisms, automated regression checks, appearance, and acceptable performance. The numerical C9 baseline/optimized performance output was not provided; do not invent a measured gain.

## Non-negotiable architectural standard

- Purpose-driven, interior-first design. Establish why a structure exists, who uses it, furniture, circulation, stairs, entrances, light, ventilation, and supports before exterior decoration. Interior and exterior must agree. Avoid arbitrary solid shapes, inaccessible chambers, floating structures, Minecraft-like blockout as a final result, meaningless duplication and generic AI-looking ornament.
- Real medieval/Gothic architectural character, human-scale proportions suitable for Roblox avatars, accessible gameplay first. Check walkability, headroom, passage width, stairs, railings, doors, foundations, overlaps and structural logic.
- Construct intact functional architecture before creating ruin variants. Damage should follow a plausible cause, with matching roof holes, fallen materials, interior exposure, water stains and locally grounded vegetation. Preserve routes, safety collision, lighting and functional mechanisms. Avoid indiscriminate debris, floating greenery or fake black panels in place of actual holes.
- Reuse accepted kits and geometry where sensible, vary buildings based on their functions. Do not redo the fortress or remove accepted visual quality to chase lower part counts.
- Implement actual Luau code, not just concepts or images. Make focused incremental changes with a separate Rojo preview and repeatable acceptance probes. Only mark a phase accepted after the user's Studio inspection. Local automated checks are not a substitute for visual or multiplayer inspection.

## Accepted phases and features to preserve

- A: cemetery and Gothic environment.
- B: masonry and Gothic openings, timber-framed Wealden house, accessible staircase/gallery, supported roof, purposeful hearth/chimney and furnishings, plausible ruin variants, fitted pointed double doors and glass windows. B7.1 was the final residential refinement.
- C1: fortress site planning, raised ancestral plaza and citadel terrace.
- C2: continuous walkable walls, supported wall stairs and safety parapets.
- C3: working portcullis, upper winch and ground guardroom controls, occupied closing-area handling, accessible guardrooms and wall connections.
- C4: four accessible watchtowers, switchback stairs, rooftop lookout, defensive arrow slits and meaningful guardroom furniture.
- C5: Gothic citadel, throne hall/dais, royal quarters and bedroom, council chamber/archive, separate stairs, fitted doors and glazed windows, relightable fireplace and connected chimney.
- C6: barracks (beds/chests), armory (doors and obstruction detection), kitchen (hearth/chimney, preparation and serving), provision storehouse (clear delivery routes).
- C7: real basement at Y=-14, four actual open stair shafts, treasury, four prison cells with independent gates, supply cellar and north escape passage. C7 formatting fix was accepted.
- C8 and C8.1: three actual roof-collapse regions, damaged battlements with safety breastwork, visibly broken glazing/furniture, grounded debris, climbing ivy and other overgrowth, six glowing ancestral stones, cold but relightable hearths, day/night preview control. User explicitly accepted the stronger C8.1 visuals.
- C9: reusable fixed-origin fortress module; conservative optimization retains geometry, collision, raycasts, prompts and lighting apart from specific shadow/touch reductions; matched baseline and optimized previews with runtime profiling and streaming.

## Verified C9 source contract (from the installer)

Read `docs/PHASE_C9_FORTRESS_OPTIMIZATION.md`, `src/server/FortressWorld.luau`, `src/server/FortressPerformance.luau`, and `fortress-c9-optimized.project.json`. Existing C9 baseline and optimized preview files are under `preview/fortress-c9/`. The accepted reusable call is:

```luau
local FortressWorld = require(script.Parent.FortressWorld)
local fortress = FortressWorld.build({ optimize = true, preview = false })
```

The module returns `Root`, `Report`, `Profile`, `Passed`, `Failed`. `preview=false` suppresses its workshop spawn, global lighting override, day/night control and server sampling; it still builds and checks the fortress. The root name is `C9 Fallen Fortress`. Build once at the fixed world coordinates; do not use `PivotTo`, arbitrary offsets, repeated builds or relocate mechanisms because callbacks use absolute coordinates. The city owns its own spawn, lighting and profiling decisions. Copy the exact sibling module mappings from the optimized project, including the cold variants:

| Module name | Existing file |
|---|---|
| MasonryKit | src/server/MasonryKit.luau |
| OpeningKit | src/server/OpeningKit.luau |
| CitadelKit | preview/fortress-ruins/ColdCitadelKit.luau |
| ServiceKit | preview/fortress-ruins/ColdServiceKit.luau |
| UndergroundKit | src/server/UndergroundKit.luau |
| FortressRuinKit | src/server/FortressRuinKit.luau |
| AdvancedFortressWear | src/server/AdvancedFortressWear.luau |
| FortressWorld | src/server/FortressWorld.luau |
| FortressPerformance | src/server/FortressPerformance.luau |

Do not silently substitute the intact hot-hearth versions. Current C9 preview streaming properties: `StreamingEnabled=true`, `StreamingMinRadius=64`, `StreamingTargetRadius=192`; provisional matched test values, not a measured optimum. No persistent whole-fortress loading. Verify streaming and new city scale in Studio.

### Fixed coordinates and terrain constraints

- X east, +Z south; surface grade Y=0. Fortress is already generated near the origin. Citadel terrace Y=6; wall walks Y=12. The north wall center is Z=-96; side wall centers X=±108; towers at X=±108, Z=±96 with 32×32 footprints. South gatehouse spans approximately X=-42..42. Main gate approach is X=0 facing south (+Z); former preview spawn (0,0.1,113).
- **Critical:** `UndergroundKit.surface` already constructs segmented ground over X=-132..132, Z=-160..129 at top Y=0. Never place a city baseplate or solid terrain across this rectangle or its underground airspace. Reserve the whole existing region and connect new ground at its outer edges. Derive the actual geometry bounds and protruding decorations from local source/runtime before placing neighboring structures.
- Four stair surface endpoints: military (-82,8), supply (82,8), citadel (80,-40), northern escape (0,-151) in X/Z; underground endpoints (-51.2,8), (51.2,8), (49.2,-40), (0,-120.2). Shafts six studs wide nominal; don't cover entrances, their railings, approaches, or the exterior escape route. Basement Y=-14. Don't let new terrain or foundations interfere with tunnels or shafts. Reserve a protected northern exit approach outside the fortress's existing meadow as well.
- Keep main gate approach aligned and walkable. The fortress already contains its own paths, masonry, ruins, decorations, safety collision, underground routes and interaction objects. Do not duplicate them.

## Next task — D1 city master planning

Implement a **separate city planning preview** (suggested names `city-masterplan.project.json`, `preview/city-masterplan/Boot.server.luau`, `src/server/CityPlan.luau`, `docs/PHASE_D1_CITY_MASTERPLAN.md`; adapt to existing repo conventions). Keep all accepted project files intact unless a minimal documented integration change is truly needed. Reuse FortressWorld once with preview=false, and assert `Failed == 0` before accepting city planning. No premature replacement of accepted assets or sprawling full-city construction.

Create an editable data-driven master plan around the accepted fortress with real walkable ground and transitions, not just a conceptual picture. City expansion should primarily extend south from the gate, with logical lateral districts. Proposed west-side river and irregular city perimeter are optional design ideas, not yet accepted geometry. Decide dimensions based on source bounds, traversal and intended future buildings; record decisions rather than guessing what the user previously approved.

- Main ceremonial/trade axis from the fortress gate to a future southern city gate; secondary streets, cross links, service lanes, future alleyways. Continuous walking surfaces, gentle transitions, clear connections and actual width/elevation data.
- Market/public square on the main axis, noble district near the fortress, residential districts, craft district (fire/smoke/noise separation), religious/cathedral and cemetery reservation, inns/merchant facilities, city wall/gate reservations and future outskirts connections. Establish supply and access routes, water/drainage and river/bridge reservations if appropriate. Provide logical frontages and entries for future footprints, and enough space for actual interiors and stairs. No fake population or unverified building counts.
- Distinguish temporary footprint markings and planning labels from real construction. Use noncolliding/nonqueryable markers; do not obstruct streets. Avoid meaningless solid placeholder buildings. Document footprint, intended purpose, access side, district, elevation, and future architectural requirements.
- Extend ground outside the fortress's occupied region, maintain real surface support, protect shafts and tunnel airspace, avoid overlapping geometry and unintended floating parts. City preview should provide a valid spawn and intentional lighting for inspection; do not change C9 lighting or controls in the accepted preview.
- Add deterministic automated D1 checks: fortress regression, reserved footprint overlaps/bounds, road graph connectivity (every district has access), ground/road continuity via raycast probes, adequate headroom and meaningful street widths, entrance/footprint clearance, protected northern escape and main gate connections, anchored parts, and no unintended collision from markers. Print `[D1 RESULT]` with actual pass/fail counts and individual failures. Automated planning checks are not a claim that all future buildings exist.
- Provide a concise design rationale, map/coordinate table, files changed, actual tool outputs and a manual Studio checklist. Do not advance to D2 without inspection approval.

## Remaining roadmap

| Phase | Scope |
|---|---|
| D1 | City master plan, terrain, district reservations and elevations |
| D2 | Road surfaces, alleyways, drainage and public infrastructure |
| D3 | Residential districts and noble estates |
| D4 | Market, merchants, inns and taverns |
| D5 | Blacksmiths, workshops and crafting facilities |
| D6 | Cathedral, religious buildings and cemetery integration |
| D7 | City walls, gates and defenses |
| D8 | Outskirts, farms and settlements |
| D9 | Urban deterioration and environmental storytelling |
| D10 | City acceptance, optimization and fortress integration |
| E | Natural landscapes and infested regions |
| F | World integration and gameplay readiness |

## Local validation workflow

Inspect existing scripts and config first. Use the existing Windows executables under `.tools` (StyLua, Selene, Luau compiler and Rojo) and project check scripts; don't install or bypass tools unnecessarily. Check for deprecated APIs (e.g., use `Enum.Font.GothamMedium` rather than deprecated `GothamSemibold`), unused identifiers and lexical shadowing. Prior fixes included three arguments to `CFrame.Angles` and renaming a local `label` parameter that shadowed a function. C7 StyLua needed a second formatting pass: format only changed files until stable (bounded, up to six passes), then run `--check`; do not suppress lint errors. Use the repository's actual Selene/Luau options and tool paths. Stop on real validation failures and fix them. Do not claim validation you did not run.

PowerShell preflight:

```powershell
cd E:\RiftHarvest
git status --short
git log -1 --oneline
Get-ChildItem .\.tools
Get-ChildItem .\scripts
Test-Path .\fortress-c9-optimized.project.json
Test-Path .\src\server\FortressWorld.luau
```

After implementing and running the repository's formatting/lint/compile checks, use (adjust if D1 filenames differ):

```powershell
python scripts/graphify.py build
if ($LASTEXITCODE -ne 0) { throw 'Graphify failed' }
.\.tools\rojo.exe build city-masterplan.project.json -o build/RiftHarvest-CityD1.rbxlx
if ($LASTEXITCODE -ne 0) { throw 'Rojo build failed' }
start .\build\RiftHarvest-CityD1.rbxlx
```

Preserve C9 baseline and optimized projects for comparison. Their Studio output labels are `[C9 RESULT]`, `[C9 PROFILE`, `[C9 BUILD`, `[C9 SERVER`, `[C9 CLIENT`. Profile results are still awaiting numerical documentation. Do not fabricate FPS, memory or part-count savings. Report any blockers explicitly. Use `git diff` to inspect the exact changed files; do not commit or push without authorization.
