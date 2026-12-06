# Rift Harvest — development plan

**Current direction (version 2): rebuild a town after a rift storm.** See `UPDATE-v2.md` for the implemented chapter. The original plan below records the foundation and longer-term milestones; rebuilding now gives that economy a concrete purpose. Each refinery delivery pays wages and contributes to four shared repairs, ending in a usable bridge and residents returning home.


## Concept

You maintain a small siphoning outpost beside an unstable rift. Crystals refill from the rift; you collect their energy, refine it into coins, and buy better equipment. Every 45 seconds, a visible 10-second pulse doubles extraction. Players can plan a trip around the pulse or race for newly recharged crystals.

The pulse is the distinguishing mechanic for this prototype. It adds a small decision without adding inventory rarity, combat, pet AI, or a second map. The working title and assets are provisional; availability and trademark clearance have not been checked.

## MVP and finish line

- One compact island, one spawn, 12 shared crystal nodes, one refinery, one workshop.
- Walk to a node and activate its prompt to gather once. Node reserves and player tanks limit extraction.
- Nodes contain 16 energy and refill 8 seconds after depletion. All players see the same reserves.
- Sell all carried energy for 3 coins each, only near the refinery.
- Four siphon tiers and four tank tiers, including the free starter tiers.
- A visible pulse landmark, countdown, tank meter, coins, feedback messages, and upgrade panel.
- Keyboard and touch interaction; native prompts also expose a gamepad binding. Complete gamepad navigation has not been validated.
- Player balances belong to the server. Invalid targets, remote spam, distant requests, dead characters, and unaffordable purchases are checked there.
- Progress lasts until the player leaves. Death keeps the current session's progress.

**The prototype is accepted when two Studio clients can gather from a shared node, sell their separate inventories, buy upgrades, observe a pulse, and respawn without errors.** See `TESTING.md`; automated checks alone do not meet this acceptance criterion.

## First player session

1. Spawn facing the crystal field, with instructions and station labels in view.
2. Gather from two or more crystals until the starter tank holds 20 energy.
3. Return to the refinery and receive 60 coins.
4. Buy the Copper siphon for exactly 60 coins and notice extraction increase from 2 to 4.
5. Experience the pulse and fill the tank more quickly.
6. Choose between another power upgrade and more carrying capacity.

Target first-upgrade time: roughly 1–2 minutes. Target all-upgrade time: roughly 5–12 minutes. These are design hypotheses to measure in playtests, not observed results. Shared-node competition, travel, and pulse timing affect them.

## Starting balance

| Tier | Siphon | Energy per activation | Price |
| --- | --- | ---: | ---: |
| 1 | Starter | 2 | Free |
| 2 | Copper | 4 | 60 |
| 3 | Prism | 7 | 180 |
| 4 | Rift | 12 | 540 |

| Tier | Tank | Capacity | Price |
| --- | --- | ---: | ---: |
| 1 | Pocket | 20 | Free |
| 2 | Field | 40 | 90 |
| 3 | Prism | 75 | 270 |
| 4 | Rift | 120 | 810 |

Extraction = minimum of free tank space, remaining node energy, and siphon power × pulse multiplier. Pulse multiplier is 2 during the active window and 1 otherwise. Selling pays energy × 3; pulse energy has the same sale price. Purchases advance one tier at a time. All paid upgrades together cost **1,950 coins**, equivalent to **650 sold energy**.

The extraction cooldown is 0.45 seconds per player across every node. Pulse accelerates extraction rather than increasing coin value per unit, so players still need to manage tank space and depletion. Adjust the tables in `Config.luau` after observing real play.

## Development milestones

| Stage | Deliverable | Gate before advancing |
| --- | --- | --- |
| 1 — Current starter | Complete gathering → selling → upgrade loop and procedural island | Studio solo, two-client, and touch checks pass |
| 2 — Reliable progress | Versioned persistent profiles, session ownership/locking, retries, autosave, shutdown saves | Reconnect, overlapping sessions, failed loads, failed saves, and migration tests |
| 3 — Game feel | Siphon mesh, crystal variants, extraction animation/beam, sound, contextual onboarding | New player understands the loop without external instructions |
| 4 — First expansion | One earned zone unlock and one new resource value | Extra zone creates a choice; early progression stays useful |
| 5 — Private release | Movement validation, device/performance pass, balancing, basic analytics | Stable longer sessions with invited testers and no known duplication routes |

Defer pets, rebirths, eggs, trading, daily rewards, monetization, and many worlds until the basic loop is enjoyable and saving is dependable. Add at most one major progression system per iteration.

For persistent profiles, do not simply write the latest table with `SetAsync`. Choose a maintained, reviewed profile solution or implement versioned data and atomic session ownership using `UpdateAsync`. Never turn a failed load into a new profile that later overwrites an existing save. Use a separate test experience and test failure cases before enabling saving publicly.

## Blender and web-development handoff

Use your Blender experience for a faceted crystal, a siphon, and the two station shells. Keep the first pass to those three asset types. Export supported meshes, import them in Studio, and check scale, collisions, and performance before replacing the graybox parts.

Keep the current anchored interaction Parts as invisible anchors and parent decorative meshes around them. `World.build` returns server-owned station references and a `NodeByPart` registry; the server must keep validating those known anchors. Decorative meshes should not become a route to client-specified rewards or prices.

Because the world is created at runtime, edits made to it during a playtest disappear on Stop. Integrate imported art into source-managed models or move to an authored map as a separate iteration. Preserve the existing node/station contract when doing so.

For the scripting workflow, treat the LocalScript as the browser and the server Script as the backend. The client sends actions. The server checks them, calculates their effects, and returns a snapshot for rendering. The shared economy module is pure business logic and can be tested outside Studio.

## Known limits

- No persistence, matchmaking configuration, gamepad UI certification, analytics, or monetization.
- The user reported that the original prototype works in Studio. The version 2 HUD/town update still needs an engine playtest.
- Proximity uses server-observed character positions. Client-owned character movement can still be exploited; add movement validation before progression has competitive or monetary value.
- Crystal competition is intentional for now, but may feel scarce in larger servers. Start private testing with two players and measure before choosing a public player cap.
- Runtime primitive art is a functional prototype, not finished production art.

Sources for implementation practice: [Roblox security boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary), [Data stores](https://create.roblox.com/docs/cloud-services/data-stores), [Studio test modes](https://create.roblox.com/docs/studio/testing-modes), [Rojo installation](https://rojo.space/docs/v7/getting-started/installation/).
