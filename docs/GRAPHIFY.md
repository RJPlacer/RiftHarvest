# Local Graphify setup

Graphify is a development tool alongside RiftHarvest. Its source is cloned into ignored `.tools/graphify-source`; RiftHarvest keeps its own Git history. The game repository has no remote configured, and no game source has been pushed to the Graphify repository.

Source: [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify). Installed release: **0.9.127**, source revision `0d369afe6710eb9dd22366fcca1ee28024083235` on its `v8` branch. Python and all dependencies are isolated in `.tools/graphify-env`.

```powershell
python scripts/graphify.py version
python scripts/graphify.py build
python scripts/graphify.py query "dodge stamina"
python scripts/graphify.py explain "DodgeService:start()"
```

Open `graphify-out/graph.html` to explore the local map. The initial scan covered all 18 game source files and generated **87 nodes, 144 edges and 9 communities**. A query for dodge/stamina successfully traced the Stamina and DodgeService connections.

The launcher explicitly disables AI backends and query logging, and uses code-only extraction. It does not scan assets or send source to an AI service. No paid API, account signup, global installation, global agent configuration, or Git hooks are required. Use `python scripts/graphify.py setup` to restore the same pinned tool on another Windows checkout; setup needs network access for the repository and free Python packages.

**Luau limitation:** Graphify currently parses `.luau` with its Lua grammar. It reports partial extraction for 12 of these files because Luau has additional syntax; two data-only modules have no extracted symbols. This graph is useful for orientation, but incomplete. These warnings are not compiler failures: the official Luau compiler, analyzer, linter and all 79 project assertions pass independently. Verify dependencies in source before changing gameplay; use `python scripts/check.py` for build validation.
