# RiftHarvest directory migration

Canonical project: `C:\RiftHarvest`.

The original Git history, all game source, unfinished scenery/dodge changes, test suites, portable tools, Blender assets, legacy prototype, and latest built place were copied together. All 185 original files were checked by SHA-256 before development resumed here. Supporting work logs were also recovered, including the successful isolated Studio geometry check: 2,272 world parts, 74 trees, 240 flowers, 2 ponds, 8 houses and 6 energy nodes.

Use `RiftHarvest.code-workspace` in this folder. The developer commands remain:

```powershell
python scripts/check.py
.\.tools\rojo.exe serve default.project.json --address 127.0.0.1
```

Open `build/RiftHarvest-Awakening.rbxlx` in Studio. An already-open place from the previous directory does not switch to this directory automatically; open the new path for subsequent work. Cloud saving remains disabled. No remote push or public publication was performed.
