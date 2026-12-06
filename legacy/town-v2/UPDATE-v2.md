# Version 2 — rebuilding gives the loop a purpose

A rift storm damaged a small town. You are its volunteer engineer. Gather crystal energy, deliver it to the refinery, earn repair wages, and help restore essential services. Better equipment helps you rebuild faster. Each delivery changes a shared place that players can see.

## Implemented in this update

- Removed the persistent center-screen message and top-center notice.
- Put brief action feedback inside a smaller left-side HUD; ordinary energy gains use the tank meter instead of repeated messages.
- Added a compact mission card. Tap its heading to expand the story; it starts collapsed.
- Reduced floating labels: crystals show labels within 18 studs, most signs within 32 studs, and signs no longer draw through everything. Removed the spawn sign that could obstruct the initial view.
- Added a cooperative, server-owned chapter with four visible town repairs.

| Repair | Energy for this project | Cumulative energy | Visible result |
| --- | ---: | ---: | --- |
| Clean water | 20 | 20 | Pump becomes blue and lights up |
| Clinic | 40 | 60 | Building and roof repaired; medical sign lights up |
| Homes | 60 | 120 | Houses restored and windows illuminated |
| Bridge | 80 | 200 | Solid crossing opens; stranded residents move home |

Only actual energy sold at the gold refinery contributes. It also pays the usual 3 coins per energy, so rebuilding does not consume the money needed for upgrades. Everyone in the server sees the same repaired town and progress. Coins and tanks remain personal. There is no client-controlled mission claim or contribution amount.

The chapter ends after 200 energy. Players can explore the completed town and crossing or continue upgrading. This is a small story prototype with a finish line; additional chapters are not implemented.

## Play this updated file

If you have custom edits in Studio, save them as a separate copy first. Stop your current test, close the old place tab, then reopen `RiftHarvest.rbxlx` from this folder. Rebuilding the file on disk does not update a place already open in Studio. Press F5.

1. The view should be clear of persistent center messages.
2. Read the compact **Restore clean water** objective at the left. Tap **TOWN MISSION +** to read its explanation.
3. Gather and deliver 20 energy. Watch the pump at the left side of the hub change; the objective should advance to the clinic.
4. Reach 60, 120, and 200 total delivered energy to finish the other repairs.
5. After the bridge opens, walk through the storm-rift landmark toward the former camp. Check that the crossing is solid and that residents have appeared by their homes.
6. In a two-client test, one player's delivery should update the other player's mission card and the shared buildings without changing the other's coin balance.

## What would make this motivating beyond one playtest?

This chapter gives the repeated actions context and visible consequences. It does not establish that gathering is fun enough for a full game. Observe whether a player notices the first repair, wants to reach the next one, and feels satisfied at the ending.

The next priorities are persistent progress, a choice of useful repairs, and more varied work such as finding replacement parts or repairing equipment. New neighborhoods should introduce a new activity or decision, rather than only increasing the number of energy deliveries. Keep the original setting and characters; the town-recovery premise is flexible enough to grow through player feedback.

Narrative rationale: [Roblox's quest-design guidance](https://create.roblox.com/docs/production/game-design/introduction-to-quest-design) recommends tying objectives to reasons, rewards, and visible progression.

## Limits

This update passes 39 automated rule/server tests and a Rojo build. The new HUD, buildings, and crossing still need your Studio playtest. The earlier version was reported working by you; that does not validate this revision.

Progress is still session-only. Personal balances reset on leaving; the shared town lasts for the current server. A fresh server or stopped Studio test starts a damaged town again. Saving is a separate upcoming milestone.
