# RiftHarvest development

The canonical project is `C:\RiftHarvest`. Keep original game source in `src/`, tests in `tests/`, and user-facing artifacts in `outputs/`. Portable development tools are ignored under `.tools/`.

For supported commands, prefer `python scripts/rtk.py` to reduce tool-output tokens:

- `python scripts/rtk.py git status`
- `python scripts/rtk.py git diff`
- `python scripts/rtk.py rg <pattern> src`
- `python scripts/rtk.py test python scripts/check.py`

Keep the full result when filtering would hide needed evidence. Use `python scripts/rtk.py bypass <command>` or `recall <id>` when required. Do not assume a shorter output means a successful command; check the exit status. RTK only reduces the command-output portion of context and its token counts are estimates.

Use `python scripts/graphify.py query "<question>"` for architecture orientation when helpful. Graphify's Luau extraction is partial; confirm relevant logic in source.

Validate game changes with `python scripts/check.py` (directly or through RTK). No game publishing, cloud-save enablement, purchases or remote pushes without the user's authorization. Never treat local/mocked tests as a complete Studio playthrough.
